package haxe.ui.styles;

import haxe.ui.core.Screen;
import haxe.ui.styles.elements.RuleElement;

@:access(haxe.ui.styles.elements.RuleElement)
class StyleCache {
    public static var enabled:Bool = true;

    public static var maxEntries:Int = 2048;

    public static var entries(default, null):Int = 0;
    public static var hits(default, null):Int = 0;
    public static var misses(default, null):Int = 0;

    private static var _buckets:Map<Int, Array<CachedStyle>> = new Map<Int, Array<CachedStyle>>();
    private static var _screenWidth:Float = -1;
    private static var _screenHeight:Float = -1;
    private static var _pixelsPerRem:Float = -1;

    public static function clear() {
        if (entries == 0) {
            return;
        }
        _buckets = new Map<Int, Array<CachedStyle>>();
        entries = 0;
    }

    public static function build(rules:Array<RuleElement>, style:Style = null):Style {
        if (style != null || enabled == false || rules.length == 0) {
            return merge(rules, style);
        }

        var hash = 17;
        for (rule in rules) {
            if (rule.isStatic() == false) {
                misses++;
                return merge(rules, null);
            }
            hash = (hash * 31 + rule.uid) & 0x3FFFFFFF;
        }

        checkScreen();
        var bucket = _buckets.get(hash);
        if (bucket != null) {
            for (entry in bucket) {
                if (entry.matches(rules)) {
                    hits++;
                    return entry.style.clone();
                }
            }
        }

        misses++;
        var result = merge(rules, null);
        if (entries >= maxEntries) {
            clear();
            bucket = null;
        }
        if (bucket == null) {
            bucket = [];
            _buckets.set(hash, bucket);
        }
        bucket.push(new CachedStyle(rules.copy(), result.clone()));
        entries++;
        return result;
    }

    private static function merge(rules:Array<RuleElement>, style:Style):Style {
        var result:Style = style;
        if (result == null) {
            result = {};
        }
        for (rule in rules) {
            result.mergeDirectives(rule.directives);
        }
        return result;
    }

    private static function checkScreen() {
        var width = Screen.instance.width;
        var height = Screen.instance.height;
        if (width != _screenWidth || height != _screenHeight || Toolkit.pixelsPerRem != _pixelsPerRem) {
            _screenWidth = width;
            _screenHeight = height;
            _pixelsPerRem = Toolkit.pixelsPerRem;
            clear();
        }
    }
}

private class CachedStyle {
    public var style:Style;

    private var _rules:Array<RuleElement>;

    public function new(rules:Array<RuleElement>, style:Style) {
        _rules = rules;
        this.style = style;
    }

    public function matches(rules:Array<RuleElement>):Bool {
        if (rules.length != _rules.length) {
            return false;
        }
        for (i in 0...rules.length) {
            if (rules[i] != _rules[i]) {
                return false;
            }
        }
        return true;
    }
}
