package haxe.ui.filters;

class Filter {
    public function new() {
    }

    public function parse(filterDetails:Array<Any>) {
        trace("WARNING: css filter '" + Type.getClassName(Type.getClass(this)) + "' has not implemented parse function");
    }

    public function equalTo(other:Filter):Bool {
        if (other == this) {
            return true;
        }
        if (other == null || Type.getClass(other) != Type.getClass(this)) {
            return false;
        }
        for (field in Type.getInstanceFields(Type.getClass(this))) {
            var value:Dynamic = Reflect.field(this, field);
            if (Reflect.isFunction(value) == false && value != Reflect.field(other, field)) {
                return false;
            }
        }
        return true;
    }

    public static function sameFilters(a:Array<Filter>, b:Array<Filter>):Bool {
        if (a == b) {
            return true;
        }
        if (a == null || b == null || a.length != b.length) {
            return false;
        }
        for (i in 0...a.length) {
            if (a[i].equalTo(b[i]) == false) {
                return false;
            }
        }
        return true;
    }

    private static function applyDefaults(params:Array<Any>, defaults:Array<Any>):Array<Any> {
        var copy:Array<Any> = [];

        if (defaults != null) {
            for (p in defaults) {
                copy.push(p);
            }
        }
        if (params != null) {
            var n:Int = 0;
            for (p in params) {
                copy[n] = p;
                n++;
            }
        }

        return copy;
    }
}