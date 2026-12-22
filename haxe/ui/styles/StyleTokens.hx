package haxe.ui.styles;

import haxe.ui.core.Component;
import haxe.ui.styles.elements.RuleElement;
import haxe.ui.styles.elements.SelectorPart;

@:access(haxe.ui.core.Component)
@:access(haxe.ui.styles.elements.RuleElement)
class StyleTokens {
    private static inline var BITS:Int = 30;
    private static inline var WORDS:Int = 4;

    private static var _classes:Map<String, Int> = new Map<String, Int>();
    private static var _nodes:Map<String, Int> = new Map<String, Int>();
    private static var _ids:Map<String, Int> = new Map<String, Int>();
    private static var _count:Int = 0;

    private static var _found0:Int = 0;
    private static var _found1:Int = 0;
    private static var _found2:Int = 0;
    private static var _found3:Int = 0;

    public static function prepareRule(rule:RuleElement) {
        if (rule.tokens != null) {
            return;
        }
        var tokens = [0, 0, 0, 0];
        var parts = rule.selector.parts;
        var part:SelectorPart = parts.length == 0 ? null : parts[parts.length - 1].parent;
        while (part != null) {
            if (part.nodeName != "*") {
                if (part.id != null) {
                    require(tokens, _ids, part.id);
                }
                if (part.nodeName != null) {
                    require(tokens, _nodes, part.nodeName);
                }
                if (part.className != null) {
                    for (name in part.classNameParts) {
                        require(tokens, _classes, name);
                    }
                }
                if (part.pseudoClass != null) {
                    require(tokens, _classes, part.pseudoClassName);
                }
            }
            part = part.parent;
        }
        rule.tokens = tokens;
    }

    private static function require(tokens:Array<Int>, map:Map<String, Int>, name:String) {
        var token = map.get(name);
        if (token == null) {
            token = _count++;
            map.set(name, token);
        }
        var bit = token % (BITS * WORDS);
        tokens[Std.int(bit / BITS)] |= 1 << (bit % BITS);
    }

    public static function readAncestors(c:Component) {
        _found0 = _found1 = _found2 = _found3 = 0;
        var p = c.parentComponent;
        while (p != null) {
            if (p._styleTokensVersion != _count) {
                readTokens(p);
            }
            _found0 |= p._styleTokens0;
            _found1 |= p._styleTokens1;
            _found2 |= p._styleTokens2;
            _found3 |= p._styleTokens3;
            p = p.parentComponent;
        }
    }

    public static inline function mayMatch(rule:RuleElement):Bool {
        var tokens = rule.tokens;
        return (tokens[0] & _found0) == tokens[0] && (tokens[1] & _found1) == tokens[1] && (tokens[2] & _found2) == tokens[2] && (tokens[3] & _found3) == tokens[3];
    }

    private static function readTokens(c:Component) {
        c._styleTokens0 = c._styleTokens1 = c._styleTokens2 = c._styleTokens3 = 0;
        for (name in c.classes) {
            addToken(c, _classes.get(name));
        }
        addToken(c, _nodes.get(c.nodeName));
        if (c.id != null) {
            addToken(c, _ids.get(c.id));
        }
        c._styleTokensVersion = _count;
    }

    private static function addToken(c:Component, token:Null<Int>) {
        if (token == null) {
            return;
        }
        var index:Int = token;
        var bit = index % (BITS * WORDS);
        var mask = 1 << (bit % BITS);
        switch (Std.int(bit / BITS)) {
            case 0: c._styleTokens0 |= mask;
            case 1: c._styleTokens1 |= mask;
            case 2: c._styleTokens2 |= mask;
            case _: c._styleTokens3 |= mask;
        }
    }
}
