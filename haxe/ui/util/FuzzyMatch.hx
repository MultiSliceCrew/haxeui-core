package haxe.ui.util;

typedef FuzzyResult<T> = {
    var item:T;
    var score:Int;
    var positions:Array<Int>;
}

class FuzzyMatch {
    public static function score(query:String, text:String):Int {
        var result = match(query, text);
        return result == null ? -1 : result.score;
    }

    public static function positions(query:String, text:String):Array<Int> {
        var result = match(query, text);
        return result == null ? [] : result.positions;
    }

    public static function match(query:String, text:String):Null<{score:Int, positions:Array<Int>}> {
        if (text == null) {
            return null;
        }
        if (query == null || query.length == 0) {
            return {score: 0, positions: []};
        }
        var q = query.toLowerCase();
        var t = text.toLowerCase();
        var found:Array<Int> = [];
        var score = 0;
        var qi = 0;
        var last = -2;
        for (ti in 0...t.length) {
            if (qi >= q.length) {
                break;
            }
            if (t.charCodeAt(ti) != q.charCodeAt(qi)) {
                continue;
            }
            var points = 1;
            if (ti == 0) {
                points += 8;
            } else {
                var previous = text.charAt(ti - 1);
                if (previous == " " || previous == "_" || previous == "-" || previous == "." || previous == "/") {
                    points += 6;
                } else if (text.charAt(ti) != t.charAt(ti) && previous == previous.toLowerCase()) {
                    points += 5;
                }
            }
            if (last == ti - 1) {
                points += 4;
            }
            score += points;
            found.push(ti);
            last = ti;
            qi++;
        }
        if (qi < q.length) {
            return null;
        }
        var index = t.indexOf(q);
        if (index >= 0) {
            score += 20 + (index == 0 ? 10 : 0);
        }
        score -= Std.int((t.length - q.length) / 4);
        return {score: score, positions: found};
    }

    public static function filter<T>(query:String, items:Array<T>, toText:T->String, limit:Int = 0):Array<FuzzyResult<T>> {
        var results:Array<FuzzyResult<T>> = [];
        var order = 0;
        var orders:Map<Int, Int> = [];
        for (item in items) {
            var result = match(query, toText(item));
            if (result != null) {
                results.push({item: item, score: result.score, positions: result.positions});
                orders.set(results.length - 1, order);
            }
            order++;
        }
        var indexed = [for (i in 0...results.length) {result: results[i], order: orders.get(i)}];
        indexed.sort(function(a, b) {
            if (a.result.score != b.result.score) {
                return b.result.score - a.result.score;
            }
            return a.order - b.order;
        });
        var sorted = [for (entry in indexed) entry.result];
        return limit > 0 && sorted.length > limit ? sorted.slice(0, limit) : sorted;
    }

    public static function highlight(text:String, positions:Array<Int>, before:String = "<b>", after:String = "</b>"):String {
        if (positions == null || positions.length == 0) {
            return text;
        }
        var buffer = new StringBuf();
        for (i in 0...text.length) {
            var marked = positions.indexOf(i) >= 0;
            if (marked) {
                buffer.add(before);
            }
            buffer.add(text.charAt(i));
            if (marked) {
                buffer.add(after);
            }
        }
        return buffer.toString();
    }
}
