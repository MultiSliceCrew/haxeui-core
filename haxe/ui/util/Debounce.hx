package haxe.ui.util;

class Debounce {
    public var delayMs:Int;
    public var pending(get, never):Bool;

    private var _callback:Void->Void;
    private var _timer:Timer = null;

    public function new(delayMs:Int, callback:Void->Void) {
        this.delayMs = delayMs;
        _callback = callback;
    }

    public function call():Void {
        cancel();
        _timer = Timer.delay(fire, delayMs);
    }

    public function flush():Void {
        if (_timer != null) {
            cancel();
            fire();
        }
    }

    public function cancel():Void {
        if (_timer != null) {
            _timer.stop();
            _timer = null;
        }
    }

    private function fire():Void {
        _timer = null;
        if (_callback != null) {
            _callback();
        }
    }

    private function get_pending():Bool {
        return _timer != null;
    }

    public static function throttle(intervalMs:Int, callback:Void->Void):Void->Void {
        var last = -1.0;
        var queued:Timer = null;
        return function() {
            var now = haxe.Timer.stamp() * 1000;
            if (last < 0 || now - last >= intervalMs) {
                last = now;
                callback();
            } else if (queued == null) {
                queued = Timer.delay(function() {
                    queued = null;
                    last = haxe.Timer.stamp() * 1000;
                    callback();
                }, Std.int(intervalMs - (now - last)));
            }
        };
    }
}
